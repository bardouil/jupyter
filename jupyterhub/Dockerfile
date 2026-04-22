FROM quay.io/jupyterhub/jupyterhub:5

# Install spawner and authenticator
RUN pip install --no-cache-dir \
        dockerspawner \
        jupyterhub-ldapauthenticator

# Install LDAP client libs (for nss/pwd lookups of LDAP users)
RUN apt-get update --yes && \
    apt-get install --yes --no-install-recommends \
        libnss-ldap \
        libpam-ldap \
        ldap-utils && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

COPY jupyterhub_config.py /srv/jupyterhub/jupyterhub_config.py

# Persistent state (DB, cookies) stored in a mounted volume at /data
VOLUME ["/data"]

CMD ["jupyterhub", "--config", "/srv/jupyterhub/jupyterhub_config.py"]
